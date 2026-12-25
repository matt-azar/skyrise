shader_type spatial;
// "The flamelets onward going, leaving behind themselves the air depicted", in seven bands of color.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength = 1.0;

varying vec3 tint;
varying float beside;

void vertex() {
	float t = TIME;
	VERTEX.y += (sin(UV.y * 9.0 - t * 0.9 + UV2.x * 1.3) * 0.28 + sin(UV.y * 21.0 - t * 1.7) * 0.10) * UV.y;
	VERTEX.z += sin(UV.y * 7.0 - t * 0.7 + UV2.x) * 0.30 * UV.y;
	tint = COLOR.rgb;
	vec3 view = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	beside = abs(dot(view, normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz)));
}

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float silk = 0.75 + 0.25 * sin(UV.x * 23.0 + sin(UV.y * 40.0 - TIME) * 0.8);
	float body = smoothstep(1.0, 0.35, across) * silk;
	float ends = smoothstep(0.0, 0.03, UV.y) * pow(clamp(1.0 - UV.y, 0.0, 1.0), 0.8);
	ALBEDO = pow(abs(tint), vec3(1.3)) * strength;
	ALPHA = body * ends * 0.8 * mix(0.45, 1.0, smoothstep(0.0, 0.4, beside));
}
