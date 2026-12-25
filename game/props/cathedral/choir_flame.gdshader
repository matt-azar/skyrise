shader_type spatial;
render_mode unshaded, shadows_disabled;
// A candle flame that leans and stretches a little, each in its own time.

void vertex() {
	float own = fract(dot(NODE_POSITION_WORLD, vec3(1.7, 0.3, 2.3)) + float(INSTANCE_ID) * 0.37) * 60.0;
	float up = VERTEX.y / 0.045;
	VERTEX.x += up * up * 0.0022 * (sin(TIME * 5.1 + own) + 0.5 * sin(TIME * 9.7 + own * 2.0));
	VERTEX.z += up * up * 0.0018 * sin(TIME * 4.3 + own * 1.7);
	VERTEX.y *= 1.0 + 0.07 * sin(TIME * 7.0 + own) + 0.04 * sin(TIME * 17.0 + own);
	UV.y = up;
}

void fragment() {
	vec3 low = vec3(0.5, 0.28, 0.22);
	vec3 high = vec3(2.3, 1.18, 0.36);
	ALBEDO = mix(low, high, smoothstep(0.02, 0.38, UV.y)) * mix(1.0, 0.72, smoothstep(0.7, 1.0, UV.y));
}
