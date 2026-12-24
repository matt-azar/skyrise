shader_type spatial;
// A small flame that leans and stretches, each in its own time.
render_mode unshaded, shadows_disabled;

varying float high;

void vertex() {
	float own = dot(NODE_POSITION_WORLD, vec3(7.1, 3.3, 5.7));
	high = VERTEX.y / 0.036;
	float lean = sin(TIME * 2.3 + own) * 0.6 + sin(TIME * 5.9 + own * 2.0) * 0.4;
	VERTEX.x += lean * 0.0035 * high * high;
	VERTEX.y *= 1.0 + 0.12 * sin(TIME * 7.7 + own) * high;
}

void fragment() {
	ALBEDO = mix(vec3(1.0, 0.62, 0.24), vec3(1.0, 0.87, 0.55), smoothstep(0.1, 0.55, high)) * mix(1.2, 2.6, smoothstep(0.0, 0.5, high));
}
