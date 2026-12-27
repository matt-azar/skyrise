shader_type spatial;
render_mode unshaded, fog_disabled;
// Film thrown on a cinema screen: soft when out of focus, never quite still,
// scratched, and melting if it stops in front of the lamp.

uniform sampler2D film : source_color, filter_linear, repeat_disable;
uniform float lamp = 0.0;
uniform float running = 0.0;
uniform float blur = 0.0;
uniform float burn = 0.0;
uniform float threaded = 0.0;
uniform float power = 1.5;
uniform vec4 shade = vec4(0.0); // Somebody in the beam: top of the head (x, y), feet (y), and the width of the head.
uniform float shaded = 0.0;

// 1 inside the outline of a person, in picture heights.
float person(vec2 at) {
	vec2 from = (at - shade.xy) * vec2(1.333, 1.0);
	float wide = shade.w;
	float head = length((from - vec2(0.0, wide * 0.62)) * vec2(1.0, 0.8)) - wide * 0.5;
	vec2 body = abs(from - vec2(0.0, wide * 1.55 + 3.0)) - vec2(wide * 0.82, 3.0) + wide * 0.5;
	float torso = length(max(body, 0.0)) + min(max(body.x, body.y), 0.0) - wide * 0.5;
	float neck = max(abs(from.x) - wide * 0.22, abs(from.y - wide * 1.3) - wide * 0.4);
	float below = from.y - (shade.z - shade.y);
	float edge = max(min(min(head, torso), neck), below);
	return smoothstep(wide * 0.12, -wide * 0.12, edge);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	float beat = floor(TIME * 16.0) * running;
	vec2 weave = (vec2(hash(vec2(beat, 1.0)), hash(vec2(beat, 2.0))) - 0.5) * vec2(0.0016, 0.0024);
	vec2 at = UV + weave;
	vec3 picture = vec3(0.0);
	float total = 0.0;
	for (int i = -2; i <= 2; i++) {
		for (int j = -2; j <= 2; j++) {
			float weight = exp(-float(i * i + j * j) * 0.3);
			picture += texture(film, at + vec2(float(i), float(j)) * (0.0009 + blur * 0.012)).rgb * weight;
			total += weight;
		}
	}
	picture /= total;
	float grain = hash(floor(UV * vec2(420.0, 315.0)) + beat * 0.37) - 0.5;
	picture = picture * (1.0 + grain * 0.22) + grain * 0.018;
	float scratch = step(0.93, hash(vec2(floor(beat / 7.0), 5.0))) *
			smoothstep(0.0016, 0.0, abs(UV.x - hash(vec2(floor(beat / 7.0), 6.0))));
	picture += scratch * 0.35;
	float speck = smoothstep(0.985, 1.0, noise(UV * vec2(40.0, 30.0) + hash(vec2(beat, 8.0)) * 90.0)) * running;
	picture = mix(picture, vec3(0.9), speck * 0.6);
	picture *= vec3(1.0, 0.95, 0.85);
	// The burn opens from the middle: brown, then a bright edge, then bare light.
	float melt = noise(UV * 7.0) * 0.3 + noise(UV * 19.0) * 0.12 + length((UV - 0.5) * vec2(1.33, 1.0));
	float front = burn * 1.5;
	if (burn > 0.0) {
		picture = mix(picture, vec3(0.32, 0.13, 0.03) * (picture + 0.35), smoothstep(front + 0.25, front, melt));
		picture = mix(picture, vec3(1.0, 0.55, 0.15), smoothstep(front + 0.035, front, melt));
		picture = mix(picture, vec3(1.0, 0.97, 0.9), smoothstep(front, front - 0.04, melt));
	}
	picture = mix(vec3(1.0, 0.96, 0.88), picture, threaded);
	// The gate has soft edges and the lamp is brightest in the middle.
	vec2 edge = smoothstep(vec2(0.0), vec2(0.012 + blur * 0.03), UV) * smoothstep(vec2(0.0), vec2(0.012 + blur * 0.03), 1.0 - UV);
	float falloff = 1.0 - 0.28 * dot(UV - 0.5, UV - 0.5) * 2.0;
	float flicker = 1.0 - 0.05 * hash(vec2(beat, 3.0)) * running;
	picture *= 1.0 - shaded * person(UV);
	ALBEDO = picture * edge.x * edge.y * falloff * flicker * lamp * power;
}
