shader_type spatial;
// Small flames, many in one mesh. Each leans and stretches in its own time.
render_mode unshaded, shadows_disabled;

uniform vec3 low : source_color = vec3(1.0, 0.34, 0.06);
uniform vec3 top : source_color = vec3(1.0, 0.62, 0.20);
uniform float bright = 1.7;
varying float high;

void vertex() {
	float own = dot(NODE_POSITION_WORLD, vec3(7.1, 3.3, 5.7)) + float(INSTANCE_ID) * 2.399;
	high = VERTEX.y / 0.036;
	float lean = sin(TIME * 1.7 + own) * 0.6 + sin(TIME * 4.3 + own * 2.0) * 0.4;
	VERTEX.x += lean * 0.0035 * high * high;
	VERTEX.y *= 1.0 + 0.12 * sin(TIME * 6.1 + own) * high;
}

void fragment() {
	ALBEDO = mix(low, top, smoothstep(0.1, 0.55, high)) * mix(1.0, bright, smoothstep(0.0, 0.5, high));
}
