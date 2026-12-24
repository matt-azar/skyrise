shader_type spatial;
render_mode unshaded, shadows_disabled;
// A small flame that leans and stretches, each in its own time.
varying float high;

void vertex() {
	float own = dot(NODE_POSITION_WORLD, vec3(7.1, 3.3, 5.7));
	high = VERTEX.y / 0.05;
	float lean = sin(TIME * 2.3 + own) * 0.6 + sin(TIME * 5.9 + own * 2.0) * 0.4;
	VERTEX.x += lean * 0.005 * high * high;
	VERTEX.y *= 1.0 + 0.12 * sin(TIME * 7.7 + own) * high;
}

void fragment() {
	ALBEDO = mix(vec3(0.95, 0.5, 0.18), vec3(1.0, 0.86, 0.55), smoothstep(0.08, 0.5, high)) * mix(1.0, 2.4, smoothstep(0.0, 0.45, high));
}
