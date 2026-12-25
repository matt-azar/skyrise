shader_type spatial;
// The ribbon of light across the finish. It parts where the player runs through, and its two halves fly off.
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform float broken = -1.0; // Seconds since then, or -1.
uniform float where = 36.0; // How far from the middle that was.
uniform vec3 color : source_color = vec3(1.0, 0.86, 0.58);

varying float out_;
varying float up;

void vertex() {
	out_ = UV.x;
	up = UV.y;
	float hang = sin((UV.x - 32.4) / 7.3 * PI);
	VERTEX.y -= hang * 0.10;
	vec3 radial = normalize(vec3(VERTEX.x, 0.0, VERTEX.z));
	vec3 along = vec3(radial.z, 0.0, -radial.x); // Onward round the lap.
	VERTEX += along * (sin(TIME * 5.0 + UV.x * 3.1) * 0.05 + sin(TIME * 8.3 - UV.x * 4.7) * 0.025) * (0.4 + hang);
	if (broken >= 0.0) {
		float side = UV.x < where ? -1.0 : 1.0;
		float loose = 1.0 - abs(UV.x - where) / 7.3;
		float t = broken;
		float wave = sin(t * 7.0 - (UV.x - where) * side * 3.0);
		VERTEX += along * (t * 3.4 * loose + wave * 0.18 * min(t, 1.0)) + radial * side * t * 0.7 * loose;
		VERTEX.y += (t * 0.9 + t * t * 0.55) * (0.35 + loose) + wave * 0.12 * min(t, 1.0);
	}
}

void fragment() {
	float core = exp(-pow(abs((up - 0.5) * 3.2), 2.0));
	float shimmer = 0.85 + 0.15 * sin(out_ * 23.0 + TIME * 6.0);
	float gone = broken < 0.0 ? 1.0 : 1.0 - smoothstep(2.0, 6.0, broken);
	ALBEDO = color * (core * 1.9 + 0.25) * shimmer * gone;
}
