shader_type spatial;
// The gold lines of the player's own constellation. Each is one quad, drawn from its first end on.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.76, 0.38);
uniform float energy = 1.1;
uniform float wide = 2.6; // Half of it, in dots at 1080.
uniform float pulse = -1.0; // A light that runs along all of them, from 0 to 1.

varying vec4 mine; // How far it is drawn, where it starts and ends, and its place among all.
varying float along;

void vertex() {
	mine = INSTANCE_CUSTOM;
	along = VERTEX.x;
	vec4 a = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0));
	vec4 b = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + MODEL_MATRIX[0].xyz, 1.0));
	vec2 way = (b.xy / max(b.w, 0.01) - a.xy / max(a.w, 0.01)) * VIEWPORT_SIZE;
	way = normalize(way + vec2(0.0001));
	vec4 here = mix(a, b, along);
	here.xy += vec2(-way.y, way.x) * VERTEX.y * wide * max(VIEWPORT_SIZE.y / 1080.0, 0.7) * 2.0 / VIEWPORT_SIZE * here.w;
	POSITION = here;
}

void fragment() {
	float s = abs(UV.y * 2.0 - 1.0) * wide;
	float body = exp(-s * s * 1.6) + exp(-s * 1.1) * 0.26;
	float shown = smoothstep(mine.x + 0.01, mine.x - 0.03, along) * smoothstep(mine.y - 0.02, mine.y + 0.03, along) * smoothstep(mine.z + 0.02, mine.z - 0.03, along);
	float run = pulse < 0.0 ? 0.0 : exp(-pow(abs((mine.w - pulse) * 16.0), 2.0)) * 4.0;
	ALBEDO = color * body * shown * energy * (1.0 + run);
}
