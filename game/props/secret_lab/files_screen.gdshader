shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_back;
// A picture thrown on the briefing room's screen, with the wear of an old print.

uniform sampler2D picture : source_color, filter_linear;
uniform float gain = 1.0;
uniform float wash = 0.0; // The room's own light on the screen
uniform float wear = 1.0; // 1 for the film, 0 for slides.
uniform float blur = 0.0;
uniform float frame = 0.0; // Changes with each frame of film.
uniform float burn = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 at = UV + (vec2(hash(vec2(frame, 1.0)), hash(vec2(frame, 2.0))) - 0.5) * 0.004 * wear;
	vec3 seen = texture(picture, at).rgb;
	if (blur > 0.02) {
		seen *= 0.2;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7854;
			seen += texture(picture, at + vec2(cos(a), sin(a) * 1.33) * blur * (i % 2 == 0 ? 0.012 : 0.02)).rgb * 0.1;
		}
	}
	if (wear > 0.0) {
		seen *= 0.93 + 0.1 * hash(vec2(frame, 3.0));
		seen = pow(seen, vec3(0.88)) - 0.005; // Old stock is soft in the shadows.
		seen += (hash(floor(at * vec2(420.0, 315.0)) + frame) - 0.5) * (0.012 + 0.16 * seen);
		for (int i = 0; i < 4; i++) { // Scratches, which stay a while and wander
			float turn = floor(frame / (7.0 + float(i) * 9.0));
			float x = hash(vec2(turn, float(i) + 10.0)) + 0.002 * sin(at.y * 9.0 + frame);
			float there = step(0.45, hash(vec2(turn, float(i) + 20.0)));
			float line = there * smoothstep(0.0016, 0.0004, abs(at.x - x)) * step(0.25, noise(vec2(float(i), at.y * 7.0 + frame * 0.6)));
			seen = mix(seen, vec3(i % 2 == 0 ? 0.95 : 0.03), line * 0.6);
		}
		for (int i = 0; i < 3; i++) { // Dust and hairs
			vec2 p = vec2(hash(vec2(frame, float(i) + 30.0)), hash(vec2(frame, float(i) + 40.0)));
			float d = length((at - p) * vec2(1.33, 1.0) + 0.012 * (noise(at * 90.0 + float(i)) - 0.5));
			seen = mix(seen, vec3(0.04), step(0.4, hash(vec2(frame, float(i) + 50.0))) * smoothstep(0.009, 0.005, d));
		}
		seen *= vec3(1.0, 0.965, 0.88);
	}
	if (burn > 0.0) {
		float d = length((UV - vec2(0.54, 0.46)) * vec2(1.33, 1.0)) + 0.2 * (noise(UV * 9.0) - 0.5) + 0.07 * (noise(UV * 31.0) - 0.5);
		float edge = burn * 0.95;
		seen = mix(seen, vec3(0.16, 0.05, 0.0), smoothstep(edge + 0.1, edge + 0.02, d));
		seen = mix(seen, vec3(0.9, 0.45, 0.1), smoothstep(edge + 0.02, edge, d));
		seen = mix(seen, vec3(1.0, 0.98, 0.92), smoothstep(edge, edge - 0.03, d));
	}
	vec2 far = UV - 0.5;
	ALBEDO = max(seen, 0.0) * (1.06 - 0.7 * dot(far, far)) * gain + wash * vec3(1.0, 0.97, 0.9);
}
