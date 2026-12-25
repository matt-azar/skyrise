shader_type spatial;
render_mode unshaded, shadows_disabled;
// A candle flame, one unit tall, drawn many times. INSTANCE_CUSTOM.x is its own time
// and INSTANCE_CUSTOM.y how well it burns, from 0 (out) to 1.

varying float high;

void vertex() {
	float own = INSTANCE_CUSTOM.x * 40.0;
	high = VERTEX.y;
	float lean = sin(TIME * 2.1 + own) * 0.6 + sin(TIME * 5.3 + own * 2.0) * 0.4;
	VERTEX.x += lean * 0.10 * high * high;
	VERTEX.y *= 1.0 + 0.10 * sin(TIME * 7.1 + own) * high;
	VERTEX *= INSTANCE_CUSTOM.y;
}

void fragment() {
	float heart = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 color = mix(vec3(1.0, 0.42, 0.10), vec3(1.0, 0.80, 0.46), smoothstep(0.1, 0.55, high) * mix(0.5, 1.0, heart));
	color = mix(vec3(0.10, 0.18, 0.55), color, smoothstep(0.0, 0.15, high));
	ALBEDO = color * mix(1.0, 2.4, smoothstep(0.0, 0.5, high));
}
