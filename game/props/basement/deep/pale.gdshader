shader_type spatial;
// Pale skin seen through a lot of water: it carries its own faint light, and its
// body bends as it swims.
render_mode unshaded, blend_mix, depth_draw_always, shadows_disabled;

uniform float shown = 1.0;
uniform vec3 skin = vec3(0.034, 0.046, 0.041);
varying float along;

void vertex() {
	along = UV.x;
	VERTEX.x += sin(TIME * 0.9 - UV.x * 4.2) * 0.75 * UV.x * UV.x;
	VERTEX.y += sin(TIME * 0.6 - UV.x * 3.0) * 0.18 * UV.x;
}

void fragment() {
	float edge = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float bands = 0.9 + 0.1 * sin(along * 60.0);
	ALBEDO = skin * (0.25 + 0.75 * edge) * bands;
	ALPHA = shown * smoothstep(0.0, 0.5, edge) * (1.0 - smoothstep(0.75, 1.0, along));
}
