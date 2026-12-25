shader_type spatial;
render_mode cull_disabled;
// A tarpaulin in three states: over something, in a heap, and up in the lifting field.

uniform float heap = 0.0;
uniform float lift = 0.0;
uniform float clock = 0.0;
uniform vec4 paint : source_color = vec4(0.36, 0.37, 0.27, 1.0);

varying vec2 weave;

void vertex() {
	vec2 p = (UV - 0.5) * 2.6;
	float r = length(p);
	vec3 up = vec3(p.x * 0.9 + 0.35, 2.25 - 0.22 * r * r + 0.16 * sin(p.x * 2.6 + clock * 0.9) * cos(p.y * 2.1 - clock * 0.7) + 0.12 * sin(clock * 0.45), p.y * 0.9 + 0.7);
	float dx = -0.44 * p.x + 0.42 * cos(p.x * 2.6 + clock * 0.9) * cos(p.y * 2.1 - clock * 0.7);
	float dz = -0.44 * p.y - 0.34 * sin(p.x * 2.6 + clock * 0.9) * sin(p.y * 2.1 - clock * 0.7);
	float arc = sin(heap * PI) * 0.7;
	VERTEX = mix(mix(VERTEX, CUSTOM0.xyz, heap) + vec3(0.0, arc, 0.0), up, lift);
	NORMAL = normalize(mix(mix(NORMAL, CUSTOM1.xyz, heap), normalize(vec3(-dx, 1.0, -dz)), lift));
	weave = UV;
}

void fragment() {
	float threads = 0.94 + 0.06 * sin(weave.x * 900.0) * sin(weave.y * 900.0);
	float hem = step(0.97, max(abs(weave.x - 0.5), abs(weave.y - 0.5)) * 2.0);
	ALBEDO = paint.rgb * threads * mix(1.0, 0.72, hem);
	ROUGHNESS = 0.95;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
