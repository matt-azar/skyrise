shader_type spatial;
// The blessed, who are lights: a small core, a halo, fine rays that turn, and a thin ring as a
// painter would draw it. One quad for each, which always faces the player.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float drift = 0.12; // How far each floats about its place, in meters.
uniform float speed = 1.0;
uniform float energy = 1.6;
uniform float rays : hint_range(0.0, 1.0) = 0.4;
uniform float ring : hint_range(0.0, 1.0) = 0.15;
uniform float core = 1.0;
uniform float least = 0.004; // The smallest it gets far away, for each meter of distance.
uniform float shown : hint_range(0.0, 1.0) = 1.0;

varying vec4 tone;
varying float phase;

void vertex() {
	phase = INSTANCE_CUSTOM.x * 6.283;
	tone = COLOR; // Its alpha is how bright this one is.
	vec3 at = MODEL_MATRIX[3].xyz;
	float t = TIME * speed;
	at += vec3(sin(t * 0.43 + phase * 3.0), sin(t * 0.61 + phase * 5.0), cos(t * 0.37 + phase * 7.0)) * drift;
	float far = distance(at, CAMERA_POSITION_WORLD);
	float size = max(length(MODEL_MATRIX[0].xyz), far * least) * (1.0 + 0.07 * sin(t * 2.3 + phase * 9.0));
	tone.a *= smoothstep(0.25, 1.2, far); // Not in the player's face.
	VERTEX = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + TIME * speed * 0.06 + phase;
	float ends = smoothstep(1.0, 0.55, r);
	float middle = exp(-r * r * 190.0) * 5.0 * core;
	float halo = exp(-r * 4.2) * 0.75;
	float fine = pow(abs(cos(a * 8.0)), 26.0) * 0.6 + pow(abs(cos(a * 4.0 + 0.4)), 60.0);
	float beams = fine * exp(-r * 3.6) * smoothstep(0.03, 0.14, r) * rays;
	float hoop = exp(-pow(abs((r - 0.42) * 46.0), 2.0)) * ring * 0.4;
	ALBEDO = (tone.rgb * (halo + beams + hoop) + mix(tone.rgb, vec3(1.0), 0.75) * middle) * ends * energy;
	ALPHA = clamp(tone.a * shown, 0.0, 1.0);
}
