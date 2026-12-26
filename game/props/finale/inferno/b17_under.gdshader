shader_type spatial;
// The shade under the one who lies staked, on the slab beneath him.
render_mode unshaded, shadows_disabled, depth_draw_never, fog_disabled;

varying vec2 at; // In his own meters: his head is at -y.

void vertex() {
	at = VERTEX.xz;
}

float bar(vec2 p, vec2 a, vec2 b) {
	vec2 way = b - a;
	return distance(p, a + way * clamp(dot(p - a, way) / dot(way, way), 0.0, 1.0));
}

void fragment() {
	float shade = exp(-pow(bar(at, vec2(0.0, -0.75), vec2(0.0, 0.05)) / 0.21, 2.0));
	float legs = min(bar(at, vec2(0.08, 0.0), vec2(0.10, 0.85)), bar(at, vec2(-0.08, 0.0), vec2(-0.10, 0.85)));
	float arms = min(bar(at, vec2(0.15, -0.5), vec2(0.70, -0.25)), bar(at, vec2(-0.15, -0.5), vec2(-0.70, -0.25)));
	shade = max(shade, exp(-pow(min(legs, arms) / 0.11, 2.0)) * 0.9);
	ALBEDO = vec3(0.006, 0.005, 0.005);
	ALPHA = shade * 0.8;
}
