shader_type spatial;
// Specks of gold in the air round the player. They drift toward what matters.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 went = vec3(0.0); // How far all have drifted.
uniform vec3 way = vec3(0.0, 1.0, 0.0); // Where to, for their tails.
uniform vec3 color : source_color = vec3(1.0, 0.86, 0.55);
uniform float wide = 16.0; // The box they fill, with the player in the middle.
uniform float energy = 0.9;
uniform float size = 0.011;

varying float shown;

void vertex() {
	vec3 own = INSTANCE_CUSTOM.xyz;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 at = own * wide + went * (0.6 + 0.8 * INSTANCE_CUSTOM.w) + sin(TIME * (0.3 + own.zxy * 0.4) + own * 40.0) * 0.25;
	at = mod(at - eye + wide * 0.5, wide) - wide * 0.5;
	float far = length(at);
	shown = smoothstep(wide * 0.5, wide * 0.3, far) * smoothstep(0.4, 1.5, far) * (0.45 + 0.55 * sin(TIME * (0.8 + own.x) + own.y * 50.0));
	vec3 back = -normalize(at);
	vec3 along = normalize(way - back * dot(way, back) + vec3(0.0001));
	vec3 aside = cross(along, back);
	float s = max(size, far * 0.0016);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(eye + at + (aside * VERTEX.x + along * VERTEX.y * 2.6) * s, 1.0));
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = color * energy * exp(-r * r * 5.0) * smoothstep(1.0, 0.8, r);
	ALPHA = clamp(shown, 0.0, 1.0);
}
