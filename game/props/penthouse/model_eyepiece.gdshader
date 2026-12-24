shader_type canvas_item;
// What the eye sees through a lens: a round picture with soft edges in the dark.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float blur = 0.0;    // 0 is sharp, 1 is well out of focus.
uniform float opening = 1.0; // 0 is shut.
uniform float shade = 0.0;   // How dark the whole screen is, while the eye moves in.
uniform float aspect = 1.7778;
uniform float marks = 1.0;   // Cross hairs.

void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0) * 2.0;
	float r = length(p);
	float edge = 0.93 * opening;
	// The lens bends a little at the edge, and splits the colors there.
	vec2 bend = p * r * r * 0.03 / vec2(aspect, 1.0) * 0.5;
	vec2 fringe = p * r * r * 0.0016 / vec2(aspect, 1.0);
	vec3 seen = vec3(0.0);
	float lod = blur * 4.2;
	float ring = blur * 0.017;
	for (int i = 0; i < 9; i++) {
		float a = float(i) * 2.3999;
		vec2 off = vec2(cos(a) / aspect, sin(a)) * ring * sqrt(float(i) / 8.0);
		vec2 at = SCREEN_UV + bend + off;
		seen.r += textureLod(screen, at + fringe, lod).r;
		seen.g += textureLod(screen, at, lod).g;
		seen.b += textureLod(screen, at - fringe, lod).b;
	}
	seen /= 9.0;
	seen *= 1.0 - 0.45 * smoothstep(0.45, 0.95, r / max(edge, 0.001));
	vec2 q = abs(p);
	float line = 0.0012;
	float cross_hair = (step(q.x, line) + step(q.y, line)) * step(0.05, r);
	float tick = step(abs(fract(r * 10.0 + 0.5) - 0.5), 0.012) * step(min(q.x, q.y), 0.012) * step(0.05, r);
	seen *= 1.0 - 0.6 * marks * clamp(cross_hair + tick, 0.0, 1.0);
	float inside = smoothstep(edge, edge - 0.02 - blur * 0.03, r);
	// A thin brass glint where the tube catches the light.
	vec3 tube = vec3(0.10, 0.07, 0.03) * smoothstep(0.03, 0.0, abs(r - edge - 0.02)) * smoothstep(-1.0, 0.8, p.y - p.x) * opening;
	COLOR = vec4(mix(tube, seen, inside), 1.0);
	COLOR.a = clamp(shade, 0.0, 1.0);
}
